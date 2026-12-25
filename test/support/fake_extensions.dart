import 'dart:async';
import 'dart:convert';

import 'package:koksha/core/extensions/extensions.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/rust/bridge/api/extensions.dart' show ExtensionUpdate;

/// The core of extensions without the core: the list is set by hand, calls are
/// recorded in [calls].
class FakeExtensions implements ExtensionsCore {
  FakeExtensions([this.items = const []]);

  List<ExtensionItem> items;
  final calls = <String>[];
  final _updates = StreamController<ExtensionUpdate>.broadcast(sync: true);
  bool heldNow = false;
  bool actionWorks = true;

  void push(String id, String kind, Object? value, {String? room}) =>
      _updates.add(ExtensionUpdate(extension_: id, roomId: room, kind: kind, json: jsonEncode(value)));

  void _change(String id, ExtensionItem Function(ExtensionItem) change) =>
      items = [for (final i in items) i.id == id ? change(i) : i];

  @override
  void open(String dataDir, String language) {}
  @override
  Stream<ExtensionUpdate> updates() => _updates.stream;
  @override
  void setAccount(KokshaClient? client) {}
  @override
  void started() => calls.add('started');
  @override
  bool held() => heldNow;
  @override
  void release() => heldNow = false;
  @override
  List<ExtensionItem> list() => items;
  @override
  ExtensionItem inspect(String source) => fakeExtension(name: source, enabled: false, allowed: false);
  @override
  String install(String source) {
    items = [...items, fakeExtension(name: source, enabled: false, allowed: false)];
    return items.last.id;
  }

  @override
  void remove(String id) => items = [
    for (final i in items)
      if (i.id != id) i,
  ];
  @override
  void allow(String id, String consent) {
    calls.add('allow $id $consent');
    _change(id, (i) => fakeExtension(name: i.name, like: i, enabled: i.enabled, allowed: true));
  }

  @override
  void enable(String id, {required bool on}) {
    calls.add('enable $id $on');
    _change(id, (i) => fakeExtension(name: i.name, like: i, enabled: on, allowed: i.allowed));
  }

  @override
  void setChats(String id, {required bool all, required List<String> chats}) =>
      calls.add('chats $id all=$all ${chats.join(',')}');
  @override
  void setValue(String id, String key, Object? value) => calls.add('set $id $key=$value');
  @override
  void ui(String id, int call, List<Object?> args) => calls.add('ui $id $call ${jsonEncode(args)}');
  @override
  void event(String id, String kind, Object? value) => calls.add('event $id $kind ${jsonEncode(value)}');
  @override
  void command(String id, String roomId, String name, String args) => calls.add('command $id $roomId $name [$args]');
  @override
  bool action(KokshaClient client, String id, String action, String eventId) {
    calls.add('action $id $action $eventId');
    return actionWorks;
  }

  @override
  List<ExtensionJournalEntry> journal(String id) => const [];
  @override
  String? source(String id) => null;
}

ExtensionItem fakeExtension({
  required String name,
  ExtensionItem? like,
  ExtensionOrigin origin = ExtensionOrigin.own,
  bool enabled = true,
  bool allowed = true,
  List<ExtensionPermission> permissions = const [],
  List<String> hosts = const [],
  bool leaks = false,
  List<ExtensionField> fields = const [],
  List<ExtensionEntry> actions = const [],
  List<ExtensionEntry> commands = const [],
  List<ExtensionEntry> callButtons = const [],
  List<ExtensionEntry> menuButtons = const [],
}) => ExtensionItem(
  id: name.toLowerCase(),
  origin: like?.origin ?? origin,
  name: name,
  icon: '🧪',
  version: '1.0',
  description: 'About $name',
  permissions: like?.permissions ?? permissions,
  hosts: like?.hosts ?? hosts,
  consent: 'rights of $name',
  enabled: enabled,
  allowed: allowed,
  running: enabled && allowed,
  worksInChats: (like?.permissions ?? permissions).any(
    (p) => p == ExtensionPermission.chatRead || p == ExtensionPermission.chatReact || p == ExtensionPermission.chatSend,
  ),
  leaksChats: like?.leaksChats ?? leaks,
  allChats: false,
  chats: const [],
  fields: like?.fields ?? fields,
  actions: like?.actions ?? actions,
  commands: like?.commands ?? commands,
  callButtons: like?.callButtons ?? callButtons,
  menuButtons: like?.menuButtons ?? menuButtons,
);
