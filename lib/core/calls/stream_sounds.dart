// Sounds of streams: someone in the call started or stopped sharing, someone
// came to watch or left. The call server does not tell who watches whom, so
// viewers say it themselves over the call data channel (topic `watch`, spec 07
// §7.8); it is heard by the sharer and by those who watch the same stream.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../sound/sound_themes.dart';
import 'calls.dart';

/// Data channel topic for viewers of streams.
const watchTopic = 'watch';

/// A changed stream may be gone for a moment: only a longer silence is its end.
const streamGoneAfter = Duration(milliseconds: 1500);

/// Lives as long as the app runs.
final streamSoundsProvider = Provider<void>((ref) {
  final ctl = ref.read(activeCallProvider.notifier);
  // Who was in the call and who of them was sharing.
  var present = const <String>{};
  final sharing = <String>{};
  final ending = <String, Timer>{};

  void forget(String id) {
    sharing.remove(id);
    ending.remove(id)?.cancel();
  }

  void follow(ActiveCall? call) {
    if (call == null) {
      present = const {};
      [...sharing, ...ending.keys].forEach(forget);
      return;
    }
    for (final p in call.participants) {
      final id = p.identity;
      if (p.screenOn || p.screenSound) {
        ending.remove(id)?.cancel();
        // Already sharing when one of us joined: not news.
        if (sharing.add(id) && present.contains(id)) ctl.sound(AppSound.streamStart);
      } else if (sharing.contains(id)) {
        ending[id] ??= Timer(streamGoneAfter, () {
          forget(id);
          ctl.sound(AppSound.streamStop);
        });
      }
    }
    present = {for (final p in call.participants) p.identity};
    // Left together with the stream: leaving has its own sound.
    sharing.difference(present).forEach(forget);
  }

  ref.listen(activeCallProvider, (_, call) => follow(call), fireImmediately: true);

  final viewers = ctl.callData.where((m) => m.topic == watchTopic).listen((m) {
    final of = m.json['of'];
    final stream = ref.read(activeCallProvider)?.participants.where((p) => p.identity == of).firstOrNull;
    if (stream == null || !(stream.local || stream.watching || stream.listening)) return;
    ctl.sound(m.json['on'] == true ? AppSound.viewerJoin : AppSound.viewerLeave);
  });

  ref.onDispose(() {
    viewers.cancel();
    for (final t in ending.values) {
      t.cancel();
    }
  });
});
