import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../app_press_area.dart';
import 'feel_scene.dart';
import 'feel_spec.dart';

/// The whole window answers what the person does: typed letters fly out, pressed buttons are thrown
/// about, everything shakes and burns. What is on is told by [spec]; without it there is only [child].
///
/// Presses are noticed here by themselves, a message field is wrapped in `AppFeelField`, places on
/// the screen are named by [AppFeelSpot]. The rest is told to the state ([maybeOf]).
class AppFeel extends StatefulWidget {
  const AppFeel({super.key, required this.spec, required this.voice, required this.child});

  final FeelSpec? spec;
  final FeelVoice voice;
  final Widget child;

  /// `null`: nothing answers now.
  static AppFeelState? maybeOf(BuildContext context) {
    final state = context.getInheritedWidgetOfExactType<_Scope>()?.state;
    return state?.widget.spec == null ? null : state;
  }

  /// All windows that answer now.
  static Iterable<AppFeelState> get everywhere => _all.where((s) => s.widget.spec != null);
  static final _all = <AppFeelState>{};

  @override
  State<AppFeel> createState() => AppFeelState();
}

// The check does not know Unicode properties.
// ignore: valid_regexps
final _pictographs = RegExp(r'\p{Extended_Pictographic}', unicode: true);

class AppFeelState extends State<AppFeel> with SingleTickerProviderStateMixin {
  late final _scene = FeelScene(widget.voice);
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ChangeNotifier();
  final _shift = ValueNotifier(Offset.zero);
  final _spots = <Object, BuildContext>{};

  /// Milliseconds of all turns of the ticker: it starts from zero every time.
  double _before = 0;
  double _now = 0;
  int _steps = 0;

  FeelSpec get spec => widget.spec!;
  FeelVoice get voice => widget.voice;

  @override
  void initState() {
    super.initState();
    AppFeel._all.add(this);
    _scene.spec = widget.spec;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scene.calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(AppFeel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec == widget.spec) return;
    _scene.spec = widget.spec;
    if (widget.spec == null) _stop();
  }

  @override
  void dispose() {
    AppFeel._all.remove(this);
    _ticker.dispose();
    _scene.dispose();
    _frame.dispose();
    _shift.dispose();
    super.dispose();
  }

  void _stop() {
    if (_ticker.isActive) _ticker.stop();
    _before = _now;
    _shift.value = Offset.zero;
    _repaint();
  }

  // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
  void _repaint() => _frame.notifyListeners();

  /// Something flies: frames are drawn until everything has landed.
  void _wake() {
    if (_ticker.isActive || !mounted) return;
    _steps = 0;
    _ticker.start();
  }

  void _tick(Duration time) {
    final ms = time.inMicroseconds / 1000;
    _now = _before + ms;
    _scene.size = context.size ?? Size.zero;
    _scene.clean = switch (rectOf(composerSpot)) {
      final r? => RRect.fromRectAndRadius(r, const Radius.circular(14)),
      null => null,
    };
    // The speed does not depend on the screen; a long pause is not caught up.
    final due = (ms * 60 / 1000).ceil();
    if (due - _steps > 6) _steps = due - 1;
    while (_steps < due) {
      _steps++;
      _scene.step(_now);
    }
    _shift.value = _scene.shift;
    _repaint();
    if (_scene.idle) _stop();
  }

  // --- Places ---

  /// The panel of the message field: [AppFeelSpot.id].
  static const composerSpot = 'composer';

  /// Where a call rings.
  static const callSpot = 'call';

  /// The place of a spot in the window; `null`: not on the screen.
  Rect? rectOf(Object id) => switch (_spots[id]) {
    final c? when c.mounted => rectAt(c.findRenderObject()),
    _ => null,
  };

  Rect? rectAt(RenderObject? box, [Rect? part]) {
    final own = context.findRenderObject();
    if (box is! RenderBox || own is! RenderBox || !box.attached || !box.hasSize) return null;
    final at = MatrixUtils.transformRect(box.getTransformTo(own), part ?? Offset.zero & box.size);
    final seen = Offset.zero & own.size;
    return seen.overlaps(at) ? at : null;
  }

  // --- What happens ---

  void _blow({double pitch = 1, double gain = 1, double shake = 0}) {
    voice.knock(pitch: pitch, gain: gain);
    _scene.shake(shake);
    _wake();
  }

  RenderPressArea? _down;
  Offset _downAt = Offset.zero;

  static RenderPressArea? _areaAt(PointerEvent e) {
    final hit = HitTestResult();
    RendererBinding.instance.hitTestInView(hit, e.position, e.viewId);
    for (final h in hit.path) {
      if (h.target case final RenderPressArea a when a.pressable) return a;
    }
    return null;
  }

  void _onDown(PointerDownEvent e) {
    if (widget.spec == null) return;
    _down = _areaAt(e);
    _downAt = e.position;
  }

  void _onUp(PointerUpEvent e) {
    final area = _down;
    _down = null;
    if (area == null || widget.spec == null || !area.attached || (e.position - _downAt).distance > kTouchSlop) return;
    final rect = rectAt(area);
    if (rect == null) return;
    // A row as wide as the window is not a button: it only sounds.
    if (rect.width < 420) {
      _scene
        ..jolt(area, rect, _now)
        ..burst(rect.center, 18, 1.2);
    }
    _blow(pitch: 0.85, gain: 0.9, shake: 5);
  }

  /// One letter of the message field.
  FeelLetter? typed(String char, Rect at) {
    _scene.strike(_now);
    _wake();
    if (char.trim().isEmpty) {
      _blow(pitch: 0.8, gain: 0.5);
      return null;
    }
    if (_isEmoji(char)) {
      final up = at.center.translate(0, -20);
      _scene
        ..pop(char, up, at.center, _now)
        ..fly(char, up);
      voice.emoji(char);
      return null;
    }
    final heavy = _scene.isHeavy(char);
    final higher = spec.combo ? 1 + _scene.combo.clamp(0, 30) * 0.018 : 1.0;
    _blow(pitch: higher * (heavy ? 0.7 : 1), gain: heavy ? 1 : 0.75, shake: heavy ? 7 : 3.5);
    return _scene.letter(char, at.center, _now);
  }

  static bool _isEmoji(String c) => _pictographs.hasMatch(c);

  void erased(List<(String, Rect)> letters) {
    if (spec.crumble) {
      for (final (c, at) in letters) {
        if (c.trim().isNotEmpty && !_isEmoji(c)) _scene.crumbleLetter(c, at.center);
      }
    }
    _blow(pitch: 0.55, gain: 0.4, shake: 1);
  }

  /// A message of so many letters goes out; it comes up over the field.
  void sent(int length) {
    if (!spec.send) return;
    final power = (length / 50).clamp(0.0, 1.0);
    final field = rectOf(composerSpot);
    final at = field == null ? _scene.size.center(Offset.zero) : field.topRight.translate(-90, -30);
    _scene
      ..burst(at, (30 + power * 90).round(), 1.3 + power)
      ..flash(0.35 + power * 0.35)
      ..wave(at, power, _now)
      ..shake(14 + power * 14);
    voice.boom(power);
    _wake();
  }

  /// A message of one emoji or a sticker flies out.
  void sentEmoji(String emoji, Rect at, {bool sticker = false}) {
    if (!spec.acts) return;
    voice.emoji(emoji);
    if (sticker) voice.act('sticker');
    _emoji(emoji, at.center, at.center, strength: 1.7, times: 2);
    _scene.shake(9);
  }

  /// Someone reacted to the message at [at].
  void reacted(String emoji, Rect at) {
    if (!spec.acts) return _blow(pitch: 0.7, gain: 0.5);
    voice.emoji(emoji);
    final place = at.bottomLeft.translate(24, -10);
    _emoji(emoji, place.translate(0, -34), place, strength: 0.8);
  }

  void _emoji(String emoji, Offset from, Offset to, {double strength = 1, int times = 1}) {
    _scene
      ..pop(emoji, from, to, _now, strength)
      ..fly(emoji, from, times);
    _wake();
  }

  /// The person answers the message at [from].
  void reply(Rect? from) {
    if (!spec.acts) return;
    voice.act('reply');
    final to = rectOf(composerSpot);
    if (from != null && to != null) _scene.stream(from.center, to.topLeft.translate(80, 16));
    _scene.shake(3);
    _wake();
  }

  /// Messages are gone: where they were and the colours of their bubbles.
  void deleted(List<(Rect, Color?)> messages) {
    if (!spec.acts) return _blow(pitch: 0.5, gain: 0.9, shake: 8);
    voice.act('delete');
    for (final (at, color) in messages.take(6)) {
      _scene.crumble(at, color);
    }
    _scene.shake(8);
    _wake();
  }

  /// A new message of another person; [at]: where it is, if it is seen.
  void arrived([Rect? at]) {
    if (!spec.calls) return;
    if (at != null) _scene.burst(at.center, 26, 1.3);
    _blow(pitch: 1.1, gain: 0.8, shake: 8);
  }

  /// A beat of a ringing call.
  void beat({required bool incoming}) {
    if (!spec.calls) return;
    if (incoming) {
      if (rectOf(callSpot) case final r?) _scene.burst(r.center, 10, 1.6);
    }
    _scene.shake(incoming ? 9 : 3.5);
    _wake();
  }

  /// A blow of the whole window.
  void quake(double by) {
    _scene.shake(by);
    _wake();
  }

  @override
  Widget build(BuildContext context) => _Scope(
    state: this,
    child: Listener(
      onPointerDown: _onDown,
      onPointerUp: _onUp,
      onPointerCancel: (_) => _down = null,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          ValueListenableBuilder(
            valueListenable: _shift,
            builder: (_, shift, child) => Transform.translate(offset: shift, transformHitTests: false, child: child),
            child: widget.child,
          ),
          if (widget.spec case final spec?) ...[
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(child: CustomPaint(painter: _ScenePainter(_scene, _frame))),
              ),
            ),
            if (spec.lines)
              const Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(child: CustomPaint(painter: _LinesPainter())),
                ),
              ),
          ],
        ],
      ),
    ),
  );
}

class _Scope extends InheritedWidget {
  const _Scope({required this.state, required super.child});

  final AppFeelState state;

  @override
  bool updateShouldNotify(_Scope oldWidget) => false;
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, Listenable frame) : super(repaint: frame);

  final FeelScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    scene.paint(canvas);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.scene != scene;
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x44000000);
    for (var y = 2.0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), paint);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) => false;
}

/// Names a place, so that something can fly from it or to it.
class AppFeelSpot extends StatefulWidget {
  const AppFeelSpot({super.key, required this.id, required this.child});

  final Object id;
  final Widget child;

  @override
  State<AppFeelSpot> createState() => _AppFeelSpotState();
}

class _AppFeelSpotState extends State<AppFeelSpot> {
  Map<Object, BuildContext>? _spots;

  void _leave(Object id) {
    if (identical(_spots?[id], context)) _spots!.remove(id);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _spots = context.dependOnInheritedWidgetOfExactType<_Scope>()?.state._spots;
    _spots?[widget.id] = context;
  }

  @override
  void didUpdateWidget(AppFeelSpot old) {
    super.didUpdateWidget(old);
    if (old.id == widget.id) return;
    _leave(old.id);
    _spots?[widget.id] = context;
  }

  @override
  void dispose() {
    _leave(widget.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
