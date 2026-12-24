// Drawings in a call: over a shared screen (board `screen:<participant>`) and
// on the common whiteboard (`board`). Messages go to everyone over the call
// data channel, encrypted with the call key
// (`ActiveCallController.sendCallData`), topic `draw`, `b` is the board:
// - `hello`: a new participant got the key; the others send them the drawings;
// - `stroke {s, a?}`: a drawing or its continuation (points starting at number
//   `from`); `a` is the real author if someone else sends it;
// - `mod {s}`: something drawn was moved, changed or locked;
// - `del {id}`, `clear`, `bg {c, p}`: erase, clear, board background;
// - `perm {m, who}`: who the sharer allows to draw on their screen. A picture
//   is an encrypted file on the server, its attachment is in the message. When
//   the call ends the drawings are erased.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart'
    show DrawActions, DrawBackground, DrawBoard, DrawBrush, DrawPattern, DrawStroke, DrawTool;
import '../messaging/attachments.dart';
import '../messaging/messaging.dart';
import '../settings/settings_store.dart';
import 'calls.dart';

/// Data channel topic for drawings.
const drawTopic = 'draw';

/// The board over a participant's shared screen.
String screenBoard(String identity) => 'screen:$identity';

/// Whose screen it is; `null` for the common board.
String? screenBoardOwner(String board) => board.startsWith('screen:') ? board.substring(7) : null;

/// The common whiteboard of the call.
const sharedBoard = 'board';

/// No more points than this per message: a long stroke is split.
const strokeChunk = 300;

/// How often the drawing in progress is sent to the others.
const drawFlush = Duration(milliseconds: 40);

/// How many own actions can be undone.
const _undoDepth = 100;

/// Who may draw on the shared screen.
enum DrawPermMode { all, none, some }

class DrawPerm {
  const DrawPerm({this.mode = DrawPermMode.all, this.allowed = const {}});

  final DrawPermMode mode;

  /// Addresses for [DrawPermMode.some].
  final Set<String> allowed;

  bool allows(String identity) => switch (mode) {
    DrawPermMode.all => true,
    DrawPermMode.none => false,
    DrawPermMode.some => allowed.contains(identity.split('|').first),
  };

  Map<String, Object?> toJson() => {'m': mode.name, 'who': allowed.toList()};

  static DrawPerm fromJson(Map<String, Object?> j) => DrawPerm(
    mode: DrawPermMode.values.where((m) => m.name == j['m']).firstOrNull ?? DrawPermMode.all,
    allowed: {if (j['who'] case final List<Object?> who) ...who.whereType<String>()},
  );
}

/// The picture whose place on the board is being chosen.
class DrawImageDraft {
  const DrawImageDraft(this.image, this.bytes);

  final ui.Image image;
  final Uint8List bytes;
}

class DrawingState {
  const DrawingState({
    this.used = const {},
    this.boardOpen = false,
    this.boardClosed = false,
    this.drawingOn,
    this.brush = const DrawBrush(),
    this.collapsed = false,
    this.myPerm = const DrawPerm(),
    this.perms = const {},
    this.placing,
  });

  /// Boards that have something on them (the drawings are in
  /// [DrawingController.board]).
  final Set<String> used;

  /// The common board is open for me.
  final bool boardOpen;

  /// I closed it: the drawings of others do not bring it back until I open it
  /// or it is cleared.
  final bool boardClosed;

  /// The common board is on the stage: opened by me or drawn on by others.
  bool get boardVisible => boardOpen || (!boardClosed && used.contains(sharedBoard));

  /// The board I am drawing on now (`null` if none).
  final String? drawingOn;
  final DrawBrush brush;

  /// The toolbar is collapsed.
  final bool collapsed;

  /// Who may draw on my screen and what others allowed on theirs.
  final DrawPerm myPerm;
  final Map<String, DrawPerm> perms;
  final DrawImageDraft? placing;

  DrawingState copyWith({
    Set<String>? used,
    bool? boardOpen,
    bool? boardClosed,
    String? Function()? drawingOn,
    DrawBrush? brush,
    bool? collapsed,
    DrawPerm? myPerm,
    Map<String, DrawPerm>? perms,
    DrawImageDraft? Function()? placing,
  }) => DrawingState(
    used: used ?? this.used,
    boardOpen: boardOpen ?? this.boardOpen,
    boardClosed: boardClosed ?? this.boardClosed,
    drawingOn: drawingOn != null ? drawingOn() : this.drawingOn,
    brush: brush ?? this.brush,
    collapsed: collapsed ?? this.collapsed,
    myPerm: myPerm ?? this.myPerm,
    perms: perms ?? this.perms,
    placing: placing != null ? placing() : this.placing,
  );
}

/// My action that can be undone.
sealed class _Undo {
  const _Undo();
}

class _Added extends _Undo {
  const _Added(this.id);
  final String id;
}

class _Changed extends _Undo {
  const _Changed(this.before);
  final DrawStroke before;
}

class _Removed extends _Undo {
  const _Removed(this.stroke, this.index);
  final DrawStroke stroke;
  final int index;
}

class _Cleared extends _Undo {
  const _Cleared(this.strokes);
  final List<DrawStroke> strokes;
}

/// How the undo ended.
enum UndoResult { done, nothing, clearUndone }

class DrawingController extends Notifier<DrawingState> {
  static const _brushKey = 'draw.brush';
  static const _permKey = 'draw.perm';

  StreamSubscription<CallDataMessage>? _sub;
  bool _greeted = false;
  final _boards = <String, DrawBoard>{};
  final _history = <String, List<_Undo>>{};

  /// What has not been sent yet: drawing → (board, how many points are already
  /// sent).
  final _pending = <String, (String board, int sent)>{};
  final _sent = <String, int>{};
  Timer? _flush;
  Timer? _saveBrush;
  final _random = Random();

  ActiveCallController get _call => ref.read(activeCallProvider.notifier);
  SettingsBackend get _store => ref.read(settingsBackendProvider);

  @override
  DrawingState build() {
    _sub = _call.callData.where((m) => m.topic == drawTopic).listen(_onMessage);
    ref.onDispose(() {
      _sub?.cancel();
      _flush?.cancel();
      _saveBrush?.cancel();
      for (final b in _boards.values) {
        b.dispose();
      }
      _boards.clear();
    });
    ref.listen<ActiveCall?>(activeCallProvider, _onCall);
    final saved = ref.watch(settingsBackendProvider).load();
    return DrawingState(
      brush: _decode(saved[_brushKey], DrawBrush.fromJson) ?? const DrawBrush(),
      myPerm: _decode(saved[_permKey], DrawPerm.fromJson) ?? const DrawPerm(),
    );
  }

  static T? _decode<T>(String? raw, T Function(Map<String, Object?>) from) {
    if (raw == null) return null;
    try {
      return from(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return null;
    }
  }

  /// Drawings of a board: the canvas listens to it directly.
  DrawBoard board(String name) => _boards.putIfAbsent(
    name,
    () => DrawBoard()
      ..onGone = (s) {
        _used(name, !board(name).isEmpty);
        // Older apps know nothing about disappearing.
        if (s.author == me) unawaited(_send({'t': 'del', 'b': name, 'id': s.id}));
      },
  );

  void _onCall(ActiveCall? prev, ActiveCall? next) {
    if (next == null) {
      // The call ended: drawings are not kept.
      _greeted = false;
      _boards.keys.toList().forEach(_drop);
      _pending.clear();
      state = DrawingState(brush: state.brush, myPerm: state.myPerm, collapsed: state.collapsed);
      return;
    }
    if (!_greeted && next.phase == CallPhase.live) {
      _greeted = true;
      unawaited(_send({'t': 'hello'}));
    }
    // The stream ended: its drawings do not carry over to the next one.
    bool shown(ActiveCall c, String identity) => c.participants.any((p) => p.identity == identity && p.screenOn);
    for (final p in prev?.participants ?? const <EngineParticipant>[]) {
      if (p.screenOn && !shown(next, p.identity)) _drop(screenBoard(p.identity));
    }
    // Another window under my stream: what was drawn on the old one is not
    // about it.
    if (prev?.sharedId != null && next.sharedId != null && prev!.sharedId != next.sharedId) clear(screenBoard(me));
    if (prev != null && !_sharing(prev) && _sharing(next)) _sendPerm();
    // And nobody can draw on it any more.
    final owner = state.drawingOn == null ? null : screenBoardOwner(state.drawingOn!);
    if (owner != null && !shown(next, owner)) state = state.copyWith(drawingOn: () => null, placing: () => null);
  }

  static bool _sharing(ActiveCall c) => c.participants.any((p) => p.local && p.screenOn);

  /// The board disappeared together with the stream or the call. The object stays: those who draw it
  /// listen to it.
  void _drop(String name) {
    _history.remove(name);
    _boards[name]?.reset();
    _used(name, false);
  }

  void _used(String name, bool on) {
    if (state.used.contains(name) == on) return;
    state = state.copyWith(
      used: on ? {...state.used, name} : ({...state.used}..remove(name)),
      boardClosed: name == sharedBoard && !on ? false : null,
    );
  }

  String get me {
    final s = ref.read(activeCallProvider);
    return s?.participants.where((p) => p.local).firstOrNull?.identity ?? 'me';
  }

  String newId() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_random.nextInt(1 << 30)}';

  // ---------- Panel ----------

  void setBrush(DrawBrush b) {
    state = state.copyWith(brush: b);
    _saveBrush?.cancel();
    final store = _store;
    _saveBrush = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(store.save(_brushKey, jsonEncode(b.toJson()))),
    );
  }

  void setTool(DrawTool t) => setBrush(state.brush.copyWith(tool: t));
  void setCollapsed(bool v) => state = state.copyWith(collapsed: v);

  /// Whether the sharer allows me to draw (the common board is open to
  /// everyone).
  bool canDraw(String board, [String? identity]) {
    final owner = screenBoardOwner(board);
    final who = identity ?? me;
    if (owner == null || owner == who) return true;
    final perm = owner == me ? state.myPerm : (state.perms[owner] ?? const DrawPerm());
    return perm.allows(who);
  }

  /// Draw on a board or stop; `false` if the sharer does not allow it.
  bool toggleDrawing(String board) {
    final on = state.drawingOn != board;
    if (on && !canDraw(board)) return false;
    state = state.copyWith(drawingOn: () => on ? board : null, placing: () => null);
    return true;
  }

  /// Open the board (with the tools at once) or close it for me.
  void openBoard(bool open) => state = state.copyWith(
    boardOpen: open,
    boardClosed: !open,
    drawingOn: () => open ? sharedBoard : (state.drawingOn == sharedBoard ? null : state.drawingOn),
  );

  /// Who may draw on my screen (remembered).
  void setPerm(DrawPerm p) {
    state = state.copyWith(myPerm: p);
    unawaited(_store.save(_permKey, jsonEncode(p.toJson())));
    _sendPerm();
  }

  void _sendPerm() => unawaited(_send({'t': 'perm', 'b': screenBoard(me), ...state.myPerm.toJson()}));

  // ---------- Drawing ----------

  Future<void> _send(Map<String, Object?> json) => _call.sendCallData(drawTopic, json);

  void _remember(String name, _Undo u) {
    final h = _history.putIfAbsent(name, () => [])..add(u);
    if (h.length > _undoDepth) h.removeAt(0);
  }

  /// My drawing was started, continued or finished.
  void draw(String name, DrawStroke s) {
    if (!canDraw(name)) return;
    final b = board(name);
    if (s.done && s.tool != DrawTool.laser) _remember(name, _Added(s.id));
    b.put(s);
    if (s.tool != DrawTool.laser) _used(name, true);
    _pending[s.id] = (name, _sent[s.id] ?? 0);
    if (s.done) {
      _flushNow();
    } else {
      _flush ??= Timer(drawFlush, _flushNow);
    }
  }

  /// Pen points are only added, so new ones are sent; shapes are sent whole.
  static bool _grows(DrawTool t) =>
      t == DrawTool.pen || t == DrawTool.marker || t == DrawTool.laser || t == DrawTool.eraser;

  void _flushNow() {
    _flush?.cancel();
    _flush = null;
    final batch = Map.of(_pending);
    _pending.clear();
    for (final MapEntry(key: id, value: (name, sent)) in batch.entries) {
      final s = _boards[name]?.find(id);
      if (s == null) continue;
      _sendStroke(name, s, from: _grows(s.tool) ? sent : 0);
      s.done ? _sent.remove(id) : _sent[id] = s.points.length;
    }
  }

  void _sendStroke(String name, DrawStroke s, {int from = 0, String? author, String type = 'stroke'}) {
    // The last part is sent even if empty: it carries the "finished" mark.
    var at = min(from, s.points.length);
    do {
      final to = min(at + strokeChunk, s.points.length);
      unawaited(_send({'t': type, 'b': name, 's': s.toJson(from: at, to: to), 'a': ?author}));
      at = to;
    } while (at < s.points.length);
  }

  void discard(String name, String id) {
    _pending.remove(id);
    _sent.remove(id);
    _remove(name, id);
  }

  void preview(String name, DrawStroke s) => board(name).put(s);

  void change(String name, DrawStroke from, DrawStroke to) {
    _remember(name, _Changed(from));
    _modify(name, to);
  }

  void _modify(String name, DrawStroke s) {
    board(name).put(s);
    _sendStroke(name, s, type: 'mod');
  }

  void remove(String name, DrawStroke s) => _remember(name, _Removed(s, _remove(name, s.id)));

  int _remove(String name, String id) {
    final b = board(name);
    final index = b.remove(id);
    _used(name, !b.isEmpty);
    unawaited(_send({'t': 'del', 'b': name, 'id': id}));
    return index;
  }

  void clear(String name) {
    final b = board(name);
    if (b.isEmpty) return;
    _remember(name, _Cleared([...b.strokes]));
    b.clear();
    _used(name, false);
    unawaited(_send({'t': 'clear', 'b': name}));
  }

  /// Undo my last action on the board.
  UndoResult undo(String name) {
    final h = _history[name] ?? [];
    final b = board(name);
    while (h.isNotEmpty) {
      switch (h.removeLast()) {
        case _Added(:final id):
          // Others have already erased it: undo what came before.
          if (b.find(id) == null) continue;
          _remove(name, id);
          return UndoResult.done;
        case _Changed(:final before):
          if (b.find(before.id) == null) continue;
          _modify(name, before);
          return UndoResult.done;
        case _Removed(:final stroke, :final index):
          _restore(name, stroke, index: max(0, index));
          return UndoResult.done;
        case _Cleared(:final strokes):
          for (final s in strokes) {
            _restore(name, s);
          }
          return UndoResult.clearUndone;
      }
    }
    return UndoResult.nothing;
  }

  void _restore(String name, DrawStroke s, {int? index}) {
    board(name).put(s, index: index);
    _used(name, true);
    _sendStroke(name, s, author: s.author == me ? null : s.author);
  }

  void setBackground(DrawBackground bg) {
    board(sharedBoard).background = bg;
    _sendBackground(sharedBoard, bg);
  }

  void _sendBackground(String name, DrawBackground bg) =>
      unawaited(_send({'t': 'bg', 'b': name, 'c': bg.color, 'p': bg.pattern.name}));

  // ---------- Pictures ----------

  /// A picture was chosen, now its place is chosen. `false` if it did not open.
  Future<bool> pickImage(Uint8List bytes) async {
    try {
      final (image, small) = await _shrink(bytes);
      state = state.copyWith(placing: () => DrawImageDraft(image, small));
      return true;
    } catch (_) {
      return false;
    }
  }

  void cancelImage() => state = state.copyWith(placing: () => null);

  /// Put the chosen picture. The others see it once it is uploaded.
  Future<void> placeImage(String name, List<ui.Offset> corners) async {
    final draft = state.placing;
    if (draft == null) return;
    var s = DrawStroke(id: newId(), author: me, tool: DrawTool.image, color: 0xFFFFFFFF, width: 4, points: corners);
    final b = board(name)..setImage(s.id, draft.image);
    b.put(s);
    _used(name, true);
    _remember(name, _Added(s.id));
    // Most likely it will be moved next.
    state = state.copyWith(placing: () => null);
    setTool(DrawTool.move);
    final client = ref.read(clientProvider);
    if (client == null) return;
    try {
      final file = await client.uploadBlob(name: 'image.png', data: draft.bytes);
      // It could have been moved or erased while uploading.
      final now = _boards[name]?.find(s.id);
      if (now == null) return;
      s = now.copyWith(file: encodeAttachment(file));
      b.put(s);
      _sendStroke(name, s);
    } catch (_) {
      _boards[name]?.remove(s.id);
      rethrow;
    }
  }

  Future<void> _fetchImage(String name, DrawStroke s) async {
    final file = s.file == null ? null : decodeAttachment(s.file!);
    final client = ref.read(clientProvider);
    if (file == null || client == null || (_boards[name]?.images.containsKey(s.id) ?? true)) return;
    try {
      final (image, _) = await _shrink(await client.downloadBlob(attachment: file));
      _boards[name]?.setImage(s.id, image);
    } catch (_) {
      // An empty frame remains: the author has the picture, we failed to
      // download it.
    }
  }

  /// At most 1600 pixels on the long side, as PNG.
  static Future<(ui.Image, Uint8List)> _shrink(Uint8List bytes) async {
    const limit = 1600;
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final source = await ui.ImageDescriptor.encoded(buffer);
    final k = min(1.0, limit / max(source.width, source.height));
    final codec = await source.instantiateCodec(targetWidth: max(1, (source.width * k).round()));
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    source.dispose();
    buffer.dispose();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return (image, png!.buffer.asUint8List());
  }

  // ---------- Others' drawings ----------

  void _onMessage(CallDataMessage m) {
    final j = m.json;
    if (j['t'] == 'hello') return _greet();
    final name = j['b'];
    if (name is! String || !(name == sharedBoard || screenBoardOwner(name) != null)) return;
    if (j['t'] == 'perm') {
      // Only the sharer decides who draws on their screen.
      if (screenBoardOwner(name) != m.identity) return;
      state = state.copyWith(perms: {...state.perms, m.identity: DrawPerm.fromJson(j)});
      if (state.drawingOn == name && !canDraw(name)) state = state.copyWith(drawingOn: () => null);
      return;
    }
    if (!canDraw(name, m.identity)) return;
    final raw = j['s'];
    switch (j['t']) {
      case 'stroke' || 'mod' when raw is Map<String, Object?>:
        final b = board(name);
        final author = j['a'] is String ? j['a']! as String : m.identity;
        final s = DrawStroke.fromJson(raw, author, before: b.find('${raw['id']}'));
        if (s == null) return;
        b.put(s);
        if (s.tool != DrawTool.laser) _used(name, true);
        if (s.tool == DrawTool.image) unawaited(_fetchImage(name, s));
      case 'del':
        final b = board(name)..remove('${j['id']}');
        _used(name, !b.isEmpty);
      case 'clear':
        board(name).clear();
        _used(name, false);
      case 'bg':
        board(name).background = DrawBackground(
          color: (j['c'] as num?)?.toInt() ?? const DrawBackground().color,
          pattern: DrawPattern.values.where((p) => p.name == j['p']).firstOrNull ?? DrawPattern.none,
        );
    }
  }

  /// A newcomer gets own drawings from each participant; those of people who
  /// left are sent by one of the remaining (with the smallest
  /// `address|device`), to avoid duplicates.
  void _greet() {
    final my = me;
    final here = {
      for (final p in ref.read(activeCallProvider)?.participants ?? const <EngineParticipant>[]) p.identity,
    };
    final first = here.isEmpty || here.every((x) => my.compareTo(x) <= 0);
    for (final MapEntry(key: name, value: b) in _boards.entries) {
      for (final s in b.strokes) {
        final mine = s.author == my;
        if (s.tool == DrawTool.laser || !(mine || (first && !here.contains(s.author)))) continue;
        if (s.tool == DrawTool.image && s.file == null) continue;
        _sendStroke(name, s.copyWith(fade: b.left(s.id)), author: mine ? null : s.author);
      }
      if (b.backgroundChosen && first) _sendBackground(name, b.background);
    }
    final call = ref.read(activeCallProvider);
    if (call != null && _sharing(call)) _sendPerm();
  }
}

/// A person's actions on the board [name].
class BoardActions implements DrawActions {
  const BoardActions(this._c, this.name, {required this.onPaste, required this.onUndo, required this.onImageError});

  final DrawingController _c;
  final String name;
  final void Function() onPaste;
  final void Function(UndoResult) onUndo;
  final void Function() onImageError;

  @override
  String get me => _c.me;
  @override
  String newId() => _c.newId();
  @override
  void draw(DrawStroke s) => _c.draw(name, s);
  @override
  void discard(String id) => _c.discard(name, id);
  @override
  void preview(DrawStroke s) => _c.preview(name, s);
  @override
  void change(DrawStroke from, DrawStroke to) => _c.change(name, from, to);
  @override
  void remove(DrawStroke s) => _c.remove(name, s);
  @override
  void undo() => onUndo(_c.undo(name));
  @override
  void placeImage(List<ui.Offset> corners) =>
      unawaited(_c.placeImage(name, corners).catchError((Object _) => onImageError()));
  @override
  void cancelImage() => _c.cancelImage();
  @override
  void pasteImage() => onPaste();
}

final drawingProvider = NotifierProvider<DrawingController, DrawingState>(DrawingController.new);
