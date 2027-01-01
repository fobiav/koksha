// Who watches whose stream. The call server does not tell it, so viewers say it themselves over the
// call data channel (topic `watch`, spec 07 §7.8): every change, and all of it to a newcomer.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import 'calls.dart';

/// Data channel topic for viewers of streams.
const watchTopic = 'watch';

class StreamViewers extends Notifier<Map<String, Set<String>>> {
  bool _greeted = false;

  ActiveCallController get _call => ref.read(activeCallProvider.notifier);

  @override
  Map<String, Set<String>> build() {
    final sub = _call.callData.where((m) => m.topic == watchTopic).listen(_onMessage);
    ref.onDispose(sub.cancel);
    ref.listen(activeCallProvider.select((c) => c?.phase), fireImmediately: true, (_, phase) {
      // Also after a lost connection: what was said meanwhile was not heard.
      final live = phase == CallPhase.live;
      if (live && !_greeted) _tell('hello');
      _greeted = live;
      if (phase == null && (stateOrNull?.isNotEmpty ?? false)) state = const {};
    });
    return const {};
  }

  void _tell(String what, {String? to}) => unawaited(
    _call
        .sendCallData(watchTopic, {
          't': what,
          'of': [
            for (final MapEntry(:key, :value) in (_call.engine?.watched ?? const <String, ScreenWatch>{}).entries)
              if (value != ScreenWatch.off) key,
          ],
        }, to: to)
        .catchError((Object e) => appLog.error('Stream, telling who watches', e)),
  );

  void _onMessage(CallDataMessage m) {
    final who = m.identity;
    switch ((m.json['t'], m.json['of'])) {
      case (final t && ('hello' || 'state'), final List<Object?> of):
        state = {
          for (final id in {...state.keys, ...of.whereType<String>()})
            id: {...?state[id]?.where((v) => v != who), if (of.contains(id)) who},
        };
        if (t == 'hello') _tell('state', to: who);
      case (_, final String of):
        final before = state[of] ?? const <String>{};
        state = {
          ...state,
          of: m.json['on'] == true ? {...before, who} : before.difference({who}),
        };
    }
  }
}

/// The sharer → the others who watch or listen to their stream, by their own words. Some of them may
/// have left the call already.
final streamViewersProvider = NotifierProvider<StreamViewers, Map<String, Set<String>>>(StreamViewers.new);

/// Those who watch the stream of a participant now, me among them.
final viewersOfProvider = Provider.family<List<String>, String>((ref, sharer) {
  final said = ref.watch(streamViewersProvider.select((all) => all[sharer])) ?? const <String>{};
  final people = ref.watch(activeCallProvider.select((c) => c?.participants)) ?? const <EngineParticipant>[];
  final me = people.where((p) => p.local).firstOrNull?.identity;
  final mine = people.any((p) => p.identity == sharer && !p.local && (p.watching || p.listening));
  return [
    for (final p in people)
      if (p.identity != sharer && (p.identity == me ? mine : said.contains(p.identity))) p.identity,
  ];
});
