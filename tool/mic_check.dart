// Temporary: the page of the microphone with a real device; the numbers go to KOKSHA_SMOKE_OUT.
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/core/calls/mic_calibration.dart';
import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/core/calls/voice_rack.dart';
import 'package:koksha/core/log.dart';
import 'package:koksha/core/rust/bridge/frb_generated.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_file.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/settings/ui/mic_test_panel.dart';
import 'package:koksha/features/settings/ui/settings_list.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();
final _out = Platform.environment['KOKSHA_SMOKE_OUT']!;
void _say(String s) {
  stdout.writeln(s);
  File(_out).writeAsStringSync('$s\n', mode: FileMode.append);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appLog.open();
  await RustLib.init();
  final settings = ThrottledSettingsBackend(await FileSettingsBackend.open());
  runApp(
    ProviderScope(
      overrides: [settingsBackendProvider.overrideWithValue(settings)],
      child: RepaintBoundary(
        key: _key,
        child: AppRoot(
          home: Consumer(
            builder: (context, ref, _) {
              ref.watch(micEffectsProvider);
              return const Material(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [MicTestPanel(), SettingsList(SettingsSection.calls), _Steps()],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _Steps extends ConsumerStatefulWidget {
  const _Steps();
  @override
  ConsumerState<_Steps> createState() => _StepsState();
}

class _StepsState extends ConsumerState<_Steps> {
  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _shot(String name) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final image = await (_key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out.$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }

  /// The loudest tenth of what comes in and goes out and the most every module takes away.
  Future<void> _measure(String what, {int seconds = 8}) async {
    final meters = ref.read(micTestProvider).meters;
    final all = <VoiceMeters>[];
    final t = Timer.periodic(const Duration(milliseconds: 50), (_) => all.add(meters.value));
    await Future<void>.delayed(Duration(seconds: seconds));
    t.cancel();
    double loud(double Function(VoiceMeters) f) {
      final v = all.map(f).toList()..sort();
      return v[v.length * 9 ~/ 10];
    }

    double most(double Function(VoiceMeters) f) => all.map(f).reduce((a, b) => a.abs() > b.abs() ? a : b);
    String n(double v) => v.toStringAsFixed(1);
    _say(
      '$what: in ${n(loud((m) => m.input))} out ${n(loud((m) => m.output))} peak ${n(all.map((m) => m.output).reduce(max))} '
      'auto ${n(ref.read(microphoneProvider).autoGain())} gate ${n(most((m) => m.gate))} deess ${n(most((m) => m.deess))} '
      'comp ${n(most((m) => m.compressor))} lim ${n(most((m) => m.limiter))}',
    );
  }

  Future<void> _voice(String name) async => File('$_out.play').writeAsStringSync(name);

  /// A click on the first text like this.
  Future<void> _tap(String text) async {
    Element? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget case RichText(text: final t) when t.toPlainText().contains(text)) {
        found = e;
        return;
      }
      e.visitChildren(visit);
    }

    _key.currentContext!.visitChildElements(visit);
    if (found == null) return _say('FAIL no text $text');
    await Scrollable.ensureVisible(found!, alignment: 0.5);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final box = found!.renderObject! as RenderBox;
    final at = box.localToGlobal(box.size.center(Offset.zero));
    GestureBinding.instance.handlePointerEvent(PointerDownEvent(pointer: 77, position: at));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    GestureBinding.instance.handlePointerEvent(PointerUpEvent(pointer: 77, position: at));
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  Future<void> _run() async {
    final store = ref.read(settingsProvider.notifier);
    try {
      await Future<void>.delayed(const Duration(seconds: 2));
      await _voice('usual');
      await Future<void>.delayed(const Duration(seconds: 10));
      await _tap('Advanced settings');
      await _tap('Calibration and voice processing');
      await _tap('Process the voice');
      await _tap('Compressor');
      await _shot('rack');
      await _tap('Record a sample');
      await Future<void>.delayed(const Duration(seconds: 5));
      await _shot('recording');
      await Future<void>.delayed(const Duration(seconds: 7));
      await _voice('silence');
      await Future<void>.delayed(const Duration(seconds: 2));
      await _measure('silence', seconds: 1);
      await _tap('Play my sample');
      await Future<void>.delayed(const Duration(seconds: 2));
      _say('sample position: ${ref.read(microphoneProvider).samplePosition()}');
      await _measure('the sample plays', seconds: 3);
      await _shot('playing');
      await _tap('Compressor');
      await _tap('Hear myself');
      await Future<void>.delayed(const Duration(seconds: 1));
      _say('hearing: ${ref.read(micListeningProvider)}, sample: ${ref.read(samplePlayerProvider)}');
    } catch (e, s) {
      _say('FAIL $e\n$s');
    }
    _say('done');
    await Future<void>.delayed(const Duration(seconds: 1));
    exit(0);
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

