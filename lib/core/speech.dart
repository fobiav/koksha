// The text and the wave of voice messages. Speech is recognised on the device
// by the core (`rust/src/speech`); its model is downloaded when it is first
// needed and can be deleted in the settings.

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'language.dart';
import 'messaging/messaging.dart';
import 'rust/bridge/api/speech.dart' as core;
import 'rust/bridge/api/speech.dart' show SpeechDownload, VoiceWave;
import 'storage/file_cache.dart';

export 'rust/bridge/api/speech.dart' show SpeechDownload, VoiceWave;

/// The core part; a fake in tests.
class SpeechCore {
  const SpeechCore();

  /// How much is downloaded, bytes.
  int get size => core.speechSize();
  bool ready(String dir) => core.speechReady(dir: dir);
  Stream<SpeechDownload> download(String dir) => core.speechDownload(dir: dir);
  Future<void> remove(String dir) => core.speechRemove(dir: dir);
  Future<String> text(String path, String dir, String language) =>
      core.speechText(path: path, dir: dir, language: language);
  Future<VoiceWave> wave(String path, int bars) => core.voiceWave(path: path, bars: bars);
}

final speechCoreProvider = Provider<SpeechCore>((_) => const SpeechCore());

/// The model of the recognition on this device.
class SpeechModel {
  const SpeechModel({this.ready = false, this.done});

  final bool ready;

  /// Bytes downloaded so far; `null`: it is not being downloaded.
  final int? done;
}

class SpeechController extends Notifier<SpeechModel> {
  @override
  SpeechModel build() {
    unawaited(_look());
    return const SpeechModel();
  }

  SpeechCore get _core => ref.read(speechCoreProvider);

  Future<String> _dir() async => '${await ref.read(dataDirProvider.future)}${Platform.pathSeparator}speech';

  Future<void> _look() async {
    final dir = await _dir();
    if (ref.mounted && state.done == null) state = SpeechModel(ready: _core.ready(dir));
  }

  Future<void>? _coming;

  /// Downloads the model if it is not here; the same download serves all who wait.
  Future<void> _need() => state.ready ? Future.value() : _coming ??= _download().whenComplete(() => _coming = null);

  Future<void> _download() async {
    state = const SpeechModel(done: 0);
    var ready = false;
    try {
      await for (final e in _core.download(await _dir())) {
        if (e.error case final error?) throw error;
        ready = e.ready;
        if (!ready) state = SpeechModel(done: e.done);
      }
    } finally {
      state = SpeechModel(ready: ready);
    }
  }

  Future<void> remove() async {
    await _last;
    await _core.remove(await _dir());
    state = const SpeechModel();
  }

  /// One message at a time: the recognition takes half of the processor.
  Future<void> _last = Future.value();

  /// What is said in a file, empty if there is no speech.
  Future<String> text(Future<File> file) async {
    await _need();
    final mine = _last.then((_) async {
      return _core.text((await file).path, await _dir(), ref.read(localeProvider).languageCode);
    });
    _last = mine.then((_) {}, onError: (_) {});
    return mine;
  }
}

final speechProvider = NotifierProvider<SpeechController, SpeechModel>(SpeechController.new);

/// The text under a voice message.
class VoiceText {
  const VoiceText({this.shown = false, this.busy = false, this.text});

  final bool shown;

  /// The text is on its way.
  final bool busy;

  /// `null`: not recognised yet; kept only while the app runs.
  final String? text;
}

class VoiceTextController extends Notifier<VoiceText> {
  VoiceTextController(this.attachment);

  final Attachment attachment;

  /// The person has pressed the button: the setting no longer decides.
  bool _touched = false;

  @override
  VoiceText build() => const VoiceText();

  /// The button: shows the text or hides it.
  Future<void> toggle() async {
    _touched = true;
    if (state.busy) return;
    if (state.shown) {
      state = VoiceText(text: state.text);
    } else {
      await _show();
    }
  }

  /// The chat is opened and texts are shown at once.
  Future<void> showAtOnce() async {
    if (_touched || state.shown || state.busy) return;
    _touched = true;
    try {
      await _show();
    } catch (_) {
      // Nobody pressed anything: the button is there to try again and see why.
    }
  }

  Future<void> _show() async {
    if (state.text == null) {
      state = const VoiceText(busy: true);
      try {
        final text = await ref.read(speechProvider.notifier).text(ref.read(attachmentFileProvider)(attachment));
        state = VoiceText(text: text);
      } catch (_) {
        state = const VoiceText();
        rethrow;
      }
    }
    state = VoiceText(shown: true, text: state.text);
  }
}

final voiceTextProvider = NotifierProvider.family<VoiceTextController, VoiceText, Attachment>(VoiceTextController.new);

/// How many bars the wave of a message has.
const voiceBars = 48;

/// Longer messages are not downloaded just for the wave: about eight minutes.
const _waveUpTo = 3 * 1024 * 1024;

/// The wave of a voice message and its length; `null`: too long.
final voiceWaveProvider = FutureProvider.autoDispose.family<VoiceWave?, Attachment>((ref, a) async {
  if (a.size.toInt() > _waveUpTo) return null;
  final file = await ref.watch(attachmentFileProvider)(a);
  final wave = await ref.watch(speechCoreProvider).wave(file.path, voiceBars);
  ref.keepAlive();
  return wave;
}, retry: (_, _) => null);
