// Extensions: the list, what they show and hear. The rights live in the core
// (`rust/src/ext`), here is only what a person sees. Nothing in this file gives
// a right by itself: "allow" and "install" are called from the windows of
// `features/extensions` after a press.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart' show Color, StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show parseColorHex;
import '../../ui/theme/custom_theme.dart';
import '../../ui/theme/decor.dart';
import '../../ui/theme/themes.dart';
import '../calls/calls.dart';
import '../calls/voice_place.dart';
import '../feel/feel.dart';
import '../language.dart';
import '../log.dart';
import '../messaging/messaging.dart';
import '../rust/bridge/api/extensions.dart' as core;
import '../rust/bridge/api/extensions.dart';

export '../rust/bridge/api/extensions.dart'
    show
        ExtensionEntry,
        ExtensionField,
        ExtensionFieldKind,
        ExtensionItem,
        ExtensionJournalEntry,
        ExtensionOption,
        ExtensionOrigin,
        ExtensionPermission,
        PublicExtension;

/// The page of this official extension is drawn by the app itself (`MicAdvancedPanel`): it shows the
/// live sound, which extensions are never given.
const microphoneExtension = 'official/microphone';

/// The functions of the core; tests put in their own.
class ExtensionsCore {
  const ExtensionsCore();

  void open(String dataDir, String language) => core.extensionsOpen(dataDir: dataDir, language: language);
  Stream<ExtensionUpdate> updates() => core.extensionsUpdates();
  void setAccount(KokshaClient? client) =>
      client == null ? core.extensionsNoAccount() : core.extensionsSetAccount(client: client);
  void started() => core.extensionsStarted();
  bool held() => core.extensionsHeld();
  void release() => core.extensionsRelease();
  List<ExtensionItem> list() => core.extensionsList();
  ExtensionItem inspect(String source) => core.extensionInspect(source: source);
  String install(String source) => core.extensionInstall(source: source);
  void remove(String id) => core.extensionRemove(id: id);
  void allow(String id, String consent) => core.extensionAllow(id: id, consent: consent);
  void enable(String id, {required bool on}) => core.extensionEnable(id: id, on_: on);
  void setChats(String id, {required bool all, required List<String> chats}) =>
      core.extensionSetChats(id: id, all: all, chats: chats);
  void setValue(String id, String key, Object? value) =>
      core.extensionSetValue(id: id, key: key, value: jsonEncode(value));
  void ui(String id, int call, List<Object?> args) => core.extensionUi(id: id, call: call, args: jsonEncode(args));
  void event(String id, String kind, Object? value) =>
      core.extensionEvent(id: id, kind: kind, value: jsonEncode(value));
  void command(String id, String roomId, String name, String args) =>
      core.extensionCommand(id: id, roomId: roomId, name: name, args: args);
  bool action(KokshaClient client, String id, String action, String eventId) =>
      core.extensionAction(client: client, id: id, action: action, eventId: eventId);
  List<ExtensionJournalEntry> journal(String id) => core.extensionJournal(id: id);
  String? source(String id) => core.extensionSource(id: id);

  Future<List<PublicExtension>?> catalogue(KokshaClient client) => core.extensionCatalogue(client: client);
  Future<ExtensionItem> offer(KokshaClient client, String owner, String name) =>
      core.extensionOffer(client: client, owner: owner, name: name);
  String installOffer(String id) => core.extensionInstallOffer(id: id);
  Future<void> check(KokshaClient client) => core.extensionsCheck(client: client);
  Future<void> publish(KokshaClient client, String id, String owner) =>
      core.extensionPublish(client: client, id: id, owner: owner);
  Future<void> setHelpers(KokshaClient client, String name, List<String> helpers) =>
      core.extensionSetHelpers(client: client, name: name, helpers: helpers);
  Future<void> unpublish(KokshaClient client, String name) => core.extensionUnpublish(client: client, name: name);
  Future<void> withdraw(KokshaClient client, String owner, String name) =>
      core.extensionWithdraw(client: client, owner: owner, name: name);
}

final extensionsCoreProvider = Provider<ExtensionsCore>((_) => const ExtensionsCore());

/// What an extension does to the look of the whole app.
class ExtensionLook {
  const ExtensionLook({this.base, required this.theme, this.decor = const AppDecor()});

  /// The built-in theme it is made for; `null` is the chosen one.
  final AppThemeId? base;
  final CustomTheme theme;

  /// The scene behind the window, lines and the font of titles.
  final AppDecor decor;

  static ExtensionLook? parse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final theme = CustomTheme.decode(jsonEncode(json), foreign: true);
    return theme == null
        ? null
        : ExtensionLook(
            base: AppThemeId.values.asNameMap()[json['base']],
            theme: theme,
            decor: AppDecor.parse(json, appFonts),
          );
  }
}

/// A window of an extension: a tree of plain nodes, drawn by `ExtensionView`.
class ExtensionWindow {
  const ExtensionWindow(this.title, this.content);

  final String title;
  final Object? content;
}

/// A small panel of an extension over the chats, for example the weather: only these fields.
class ExtensionPanel {
  const ExtensionPanel({
    required this.icon,
    required this.title,
    required this.text,
    required this.side,
    required this.cells,
    required this.press,
  });

  final String icon;
  final String title;
  final String text;

  /// At the right edge.
  final String side;

  /// With them the panel is a card: what is above, the icon, what is below.
  final List<({String top, String icon, String bottom})> cells;

  /// The function of the extension a press calls.
  final Object? press;

  static ExtensionPanel? parse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    String text(Object? v, int max) {
      final s = v is String || v is num ? '$v'.replaceAll(RegExp(r'\s+'), ' ').trim() : '';
      return s.characters.take(max).toString();
    }

    final cells = json['cells'];
    final panel = ExtensionPanel(
      icon: text(json['icon'], 12),
      title: text(json['title'], 30),
      text: text(json['text'], 80),
      side: text(json['side'], 30),
      cells: [
        if (cells is List)
          for (final c in cells.take(6))
            if (c is Map) (top: text(c['top'], 8), icon: text(c['icon'], 12), bottom: text(c['bottom'], 8)),
      ],
      press: json['onPress'],
    );
    return panel.title.isEmpty && panel.text.isEmpty ? null : panel;
  }
}

/// A mode of the app an extension turns on and off: a switch by the name of the app. While it is on,
/// the mark of the app takes [color], so the mode is seen at once.
class ExtensionMode {
  const ExtensionMode({
    required this.title,
    required this.icon,
    required this.color,
    required this.caps,
    required this.on,
    required this.words,
    required this.change,
  });

  final String title;
  final String icon;
  final Color color;

  /// The name of the app in capitals.
  final bool caps;
  final bool on;

  /// The switch as two words, off and on, instead of the emoji.
  final (String, String)? words;

  /// The function of the extension a press calls.
  final Object? change;

  static ExtensionMode? parse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final title = '${json['title'] ?? ''}'.trim().characters.take(30).toString();
    final color = parseColorHex('${json['color'] ?? ''}');
    return title.isEmpty || color == null
        ? null
        : ExtensionMode(
            title: title,
            icon: '${json['icon'] ?? ''}'.characters.take(1).toString(),
            color: color,
            caps: json['caps'] == true,
            on: json['on'] == true,
            words: switch (json['words']) {
              [final String off, final String on] when off.isNotEmpty && on.isNotEmpty => (
                off.characters.take(14).toString(),
                on.characters.take(14).toString(),
              ),
              _ => null,
            },
            change: json['onChange'],
          );
  }
}

/// Things that have to be told once.
class ExtensionToast {
  ExtensionToast(this.extension, this.text);

  final String extension;
  final String text;
}

class ExtensionDraft {
  ExtensionDraft(this.roomId, this.text);

  final String roomId;
  final String text;
}

class ExtensionsState {
  const ExtensionsState({
    this.items = const [],
    this.held = false,
    this.looks = const {},
    this.effects = const {},
    this.feels = const {},
    this.windows = const {},
    this.panels = const {},
    this.modes = const {},
    this.notes = const {},
    this.toast,
    this.draft,
    this.asking = false,
  });

  final List<ExtensionItem> items;

  /// They wait because the previous start of the app has failed.
  final bool held;

  final Map<String, ExtensionLook> looks;
  final Map<String, Map<String, dynamic>> effects;

  /// How the app answers actions, see [Feel].
  final Map<String, Feel> feels;
  final Map<String, ExtensionWindow> windows;
  final Map<String, ExtensionPanel> panels;
  final Map<String, ExtensionMode> modes;

  /// Under messages: message → extension → text.
  final Map<String, Map<String, String>> notes;
  final ExtensionToast? toast;
  final ExtensionDraft? draft;

  /// A window with the rights is open: nothing of any extension may be on the
  /// screen, so it can neither cover the window nor repaint it.
  final bool asking;

  ExtensionItem? item(String id) => items.where((i) => i.id == id).firstOrNull;
  Iterable<ExtensionItem> get running => items.where((i) => i.running);

  /// The look on the screen: of the extension turned on last.
  ExtensionLook? get look => asking ? null : looks.values.lastOrNull;
  ExtensionMode? get mode => asking ? null : modes.values.lastOrNull;
  Feel? get feel => asking ? null : feels.values.lastOrNull;

  ExtensionsState copyWith({
    List<ExtensionItem>? items,
    bool? held,
    Map<String, ExtensionLook>? looks,
    Map<String, Map<String, dynamic>>? effects,
    Map<String, Feel>? feels,
    Map<String, ExtensionWindow>? windows,
    Map<String, ExtensionPanel>? panels,
    Map<String, ExtensionMode>? modes,
    Map<String, Map<String, String>>? notes,
    ExtensionToast? toast,
    ExtensionDraft? draft,
    bool? asking,
  }) => ExtensionsState(
    items: items ?? this.items,
    held: held ?? this.held,
    looks: looks ?? this.looks,
    effects: effects ?? this.effects,
    feels: feels ?? this.feels,
    windows: windows ?? this.windows,
    panels: panels ?? this.panels,
    modes: modes ?? this.modes,
    notes: notes ?? this.notes,
    toast: toast ?? this.toast,
    draft: draft ?? this.draft,
    asking: asking ?? this.asking,
  );
}

/// How long the app has to live for its start to count as a good one.
const _settled = Duration(seconds: 12);

/// When to look for new versions in the catalogue.
const _firstCheck = Duration(seconds: 30);
const _checkEvery = Duration(hours: 6);

/// Notes kept under messages.
const _notesMax = 500;

class ExtensionsNotifier extends Notifier<ExtensionsState> {
  ExtensionsCore get _core => ref.read(extensionsCoreProvider);

  @override
  ExtensionsState build() => const ExtensionsState();

  /// Opens the list and starts what is turned on. Called once, by the services
  /// of the app: interface tests do without extensions.
  void start(String dataDir) {
    _core.open(dataDir, ref.read(localeProvider).languageCode);
    listenSelf((_, s) => ref.read(feelProvider.notifier).set(s.feel));
    final updates = _core.updates().listen(_hear);
    final settled = Timer(_settled, _core.started);
    final first = Timer(_firstCheck, check);
    final checks = Timer.periodic(_checkEvery, (_) => check());
    ref
      ..onDispose(updates.cancel)
      ..onDispose(settled.cancel)
      ..onDispose(first.cancel)
      ..onDispose(checks.cancel)
      ..listen(localeProvider, (_, l) {
        _core.open(dataDir, l.languageCode);
        read();
      })
      ..listen(clientProvider, (_, c) {
        _core.setAccount(c);
        state = state.copyWith(notes: {});
      }, fireImmediately: true)
      ..listen(activeCallProvider.select((c) => c != null), (_, inCall) {
        for (final i in state.running) {
          _core.event(i.id, 'call', {'active': inCall});
        }
      });
    read();
  }

  void read() {
    final items = _core.list();
    // What is not running shows nothing.
    final on = {
      for (final i in items)
        if (i.running) i.id,
    };
    Map<String, T> kept<T>(Map<String, T> all) => {
      for (final e in all.entries)
        if (on.contains(e.key)) e.key: e.value,
    };
    state = state.copyWith(
      items: items,
      held: _core.held(),
      looks: kept(state.looks),
      effects: kept(state.effects),
      feels: kept(state.feels),
      windows: kept(state.windows),
      panels: kept(state.panels),
      modes: kept(state.modes),
    );
    ref.read(voicePlaceProvider.notifier).keep(on);
    ref.read(controlTuningProvider.notifier).keep(on);
    _reportControl();
  }

  ProviderSubscription<Map<String, Object?>>? _control;

  static bool _hearsControl(ExtensionItem i) => i.running && i.permissions.contains(ExtensionPermission.control);

  /// Remote control is measured only while somebody listens.
  void _reportControl() {
    final needed = state.items.any(_hearsControl);
    if (!needed) {
      _control?.close();
      _control = null;
    } else {
      _control ??= ref.listen(controlReportProvider, (_, now) {
        for (final i in state.items.where(_hearsControl)) {
          _core.event(i.id, 'control', now);
        }
      });
    }
  }

  static Map<String, T> _with<T>(Map<String, T> all, String key, T? value) {
    // The last changed one is the last in the map.
    final next = {...all}..remove(key);
    if (value != null) next[key] = value;
    return next;
  }

  void _hear(ExtensionUpdate u) {
    final Object? value;
    try {
      value = jsonDecode(u.json);
    } on FormatException {
      return;
    }
    final id = u.extension_;
    switch (u.kind) {
      case 'changed':
        read();
      case 'stopped':
        state = state.copyWith(
          looks: _with(state.looks, id, null),
          effects: _with(state.effects, id, null),
          feels: _with(state.feels, id, null),
          windows: _with(state.windows, id, null),
          panels: _with(state.panels, id, null),
          modes: _with(state.modes, id, null),
        );
        ref.read(voicePlaceProvider.notifier).set(id, null);
        ref.read(controlTuningProvider.notifier).set(id, null);
      case 'look':
        state = state.copyWith(looks: _with(state.looks, id, ExtensionLook.parse(value)));
      case 'effect':
        state = state.copyWith(effects: _with(state.effects, id, value is Map<String, dynamic> ? value : null));
      case 'feel':
        state = state.copyWith(feels: _with(state.feels, id, Feel.parse(value)));
      case 'voice':
        ref.read(voicePlaceProvider.notifier).set(id, VoicePlace.parse(value));
      case 'control':
        ref.read(controlTuningProvider.notifier).set(id, ControlTuning.parse(value));
      case 'mode':
        state = state.copyWith(modes: _with(state.modes, id, ExtensionMode.parse(value)));
      case 'panel':
        state = state.copyWith(panels: _with(state.panels, id, ExtensionPanel.parse(value)));
      case 'window':
        state = state.copyWith(
          windows: _with(
            state.windows,
            id,
            value is Map<String, dynamic> ? ExtensionWindow('${value['title'] ?? ''}', value['content']) : null,
          ),
        );
      case 'toast':
        state = state.copyWith(toast: ExtensionToast(id, '$value'));
      case 'draft' when u.roomId != null:
        state = state.copyWith(draft: ExtensionDraft(u.roomId!, '$value'));
      case 'note' when value is Map<String, dynamic>:
        _note(id, '${value['message']}', '${value['text'] ?? ''}');
    }
  }

  void _note(String id, String message, String text) {
    final under = _with(state.notes[message] ?? const <String, String>{}, id, text.isEmpty ? null : text);
    final notes = _with(state.notes, message, under.isEmpty ? null : under);
    if (notes.length > _notesMax) notes.remove(notes.keys.first);
    state = state.copyWith(notes: notes);
  }

  void closeNote(String id, String message) => _note(id, message, '');

  void closeWindow(String id) {
    state = state.copyWith(windows: _with(state.windows, id, null));
    _core.event(id, 'close', null);
  }

  /// The switch of the shown mode.
  void switchMode(bool on) {
    final id = state.modes.keys.lastOrNull;
    if (id != null) ui(id, state.modes[id]!.change, [on]);
  }

  void ui(String id, Object? call, List<Object?> args) {
    if (call case {'call': final int number} when !state.asking) _core.ui(id, number, args);
  }

  void button(String id, String button) => _core.event(id, 'button', button);

  /// The extension that knows `/name`, if the text is a command.
  ExtensionItem? commandOf(String text) {
    final name = _command(text).$1;
    return name == null ? null : state.running.where((i) => i.commands.any((c) => c.id == name)).firstOrNull;
  }

  static (String?, String) _command(String text) {
    final m = RegExp(r'^/([a-z0-9-]+)(?:\s+([\s\S]*))?$').firstMatch(text.trim());
    return (m?.group(1), m?.group(2) ?? '');
  }

  bool command(String roomId, String text) {
    final owner = commandOf(text);
    if (owner == null) return false;
    final (name, args) = _command(text);
    _core.command(owner.id, roomId, name!, args);
    return true;
  }

  /// `false`: this message is not for extensions.
  bool action(KokshaClient client, String id, String action, String message) =>
      _core.action(client, id, action, message);

  void setAsking({required bool on}) => state = state.copyWith(asking: on);

  void release() {
    _core.release();
    read();
  }

  ExtensionItem inspect(String source) => _core.inspect(source);

  String install(String source) {
    final id = _core.install(source);
    appLog.add('Extensions', 'installed $id');
    read();
    return id;
  }

  /// Looks for new versions of installed ones. They are only shown: the person
  /// updates them. The list hears of changes by itself.
  Future<void> check() async {
    final client = ref.read(clientProvider);
    if (client == null || !state.items.any((i) => i.origin == ExtensionOrigin.public)) return;
    try {
      await _core.check(client);
    } on Object catch (e) {
      appLog.add('Extensions', 'no new versions seen: $e');
    }
  }

  /// Installs what `offer` of the core has shown.
  String installOffer(ExtensionItem offer) {
    final id = _core.installOffer(offer.id);
    appLog.add('Extensions', 'installed $id ${offer.version}');
    read();
    return id;
  }

  void allow(ExtensionItem item) {
    _core.allow(item.id, item.consent);
    appLog.add('Extensions', 'allowed ${item.id} ${item.version}: ${item.consent}');
    read();
  }

  void enable(String id, {required bool on}) {
    _core.enable(id, on: on);
    read();
  }

  void remove(String id) {
    _core.remove(id);
    read();
  }

  void setChats(String id, {required bool all, required List<String> chats}) {
    _core.setChats(id, all: all, chats: chats);
    read();
  }

  void setValue(String id, String key, Object? value) {
    _core.setValue(id, key, value);
    read();
  }

  List<ExtensionJournalEntry> journal(String id) => _core.journal(id);
  String? source(String id) => _core.source(id);
}

/// Extensions published on the server; `null`: it has no catalogue.
final catalogueProvider = FutureProvider.autoDispose<List<PublicExtension>?>((ref) async {
  final client = ref.watch(clientProvider);
  return client == null ? null : ref.watch(extensionsCoreProvider).catalogue(client);
});

final extensionsProvider = NotifierProvider<ExtensionsNotifier, ExtensionsState>(ExtensionsNotifier.new);
